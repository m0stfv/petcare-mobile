from pathlib import Path
from contextlib import asynccontextmanager
from io import BytesIO

import torch
from torchvision import models, transforms
from PIL import Image, ImageOps, UnidentifiedImageError
from fastapi import FastAPI, UploadFile, File, HTTPException
from starlette.concurrency import run_in_threadpool

BASE_DIR = Path(__file__).resolve().parent
MODEL_DIR = BASE_DIR / "models"

DEVICE = torch.device("cpu")
MAX_IMAGE_SIZE = 10 * 1024 * 1024

LABELS = {
    "dog": [
        "Dermatitis",
        "Fungal_infections",
        "Healthy",
        "Hypersensitivity",
        "demodicosis",
        "ringworm"
    ],
    "cat": [
        "Flea_Allergy",
        "Health",
        "Ringworm",
        "Scabies"
    ]
}

MODEL_FILES = {
    "dog": MODEL_DIR / "dog_model.pth",
    "cat": MODEL_DIR / "cat_model.pth"
}

TRANSFORM = transforms.Compose([
    transforms.Resize(256),
    transforms.CenterCrop(224),
    transforms.ToTensor(),
    transforms.Normalize(
        mean=[0.485, 0.456, 0.406],
        std=[0.229, 0.224, 0.225]
    )
])

MODELS = {}


def load_model(species):
    model = models.resnet50(weights=None)

    model.fc = torch.nn.Linear(
        model.fc.in_features,
        len(LABELS[species])
    )

    checkpoint = torch.load(
        MODEL_FILES[species],
        map_location=DEVICE,
        weights_only=True
    )

    if species == "cat":
        checkpoint = checkpoint["model_state_dict"]

    model.load_state_dict(checkpoint, strict=True)
    model.to(DEVICE)
    model.eval()

    with torch.inference_mode():
        output = model(torch.zeros(1, 3, 224, 224))

        if output.shape != (1, len(LABELS[species])):
            raise RuntimeError("Invalid model output shape")

        if not torch.isfinite(output).all():
            raise RuntimeError("Invalid model output values")

    return model


@asynccontextmanager
async def lifespan(app):
    for species in LABELS:
        print(f"Loading {species} model...")
        MODELS[species] = load_model(species)
        print(f"{species.upper()} MODEL READY")

    yield

    MODELS.clear()


app = FastAPI(
    title="PetCare AI Service",
    version="6.0.0",
    lifespan=lifespan
)


@app.get("/health")
def health():
    return {
        "success": True,
        "service": "PetCare AI Service",
        "version": "6.0.0",
        "device": str(DEVICE),
        "models": {
            species: "ready" if species in MODELS else "unavailable"
            for species in LABELS
        }
    }


def predict_image(species, content):
    with Image.open(BytesIO(content)) as image:
        if image.width * image.height > 40000000:
            raise ValueError("Image dimensions too large")

        image = ImageOps.exif_transpose(image).convert("RGB")
        tensor = TRANSFORM(image).unsqueeze(0).to(DEVICE)

    with torch.inference_mode():
        output = MODELS[species](tensor)
        probabilities = torch.softmax(output, dim=1)[0]

    if not torch.isfinite(probabilities).all():
        raise RuntimeError("Invalid prediction")

    scores = {
        label: float(probabilities[i])
        for i, label in enumerate(LABELS[species])
    }

    if species == "dog":
        scores["Fungal Infections"] = (
            scores.pop("Fungal_infections")
            + scores.pop("ringworm")
        )
        scores["Demodicosis"] = scores.pop("demodicosis")

    ranked = sorted(
        scores.items(),
        key=lambda item: item[1],
        reverse=True
    )

    label, score = ranked[0]

    if label in ("Healthy", "Health"):
        result = "No supported skin condition identified"
    else:
        result = label.replace("_", " ")

    return {
        "success": True,
        "species": species,
        "model_version": "V6",
        "prediction": result,
        "model_score": round(score * 100, 2),
        "screening_only": True,
        "diagnosis_confirmed": False,
        "recommend_vet": True,
        "disclaimer": (
            "Experimental skin screening only. "
            "Model scores are not clinical probabilities. "
            "This result cannot confirm or exclude disease."
        )
    }


@app.post("/predict/{species}")
async def predict(species: str, file: UploadFile = File(...)):
    species = species.lower()

    if species not in MODELS:
        raise HTTPException(
            status_code=400,
            detail="Supported species: dog, cat"
        )

    content = await file.read(MAX_IMAGE_SIZE + 1)

    if len(content) > MAX_IMAGE_SIZE:
        raise HTTPException(
            status_code=413,
            detail="Image exceeds 10 MB"
        )

    try:
        return await run_in_threadpool(
            predict_image, species, content
        )
    except (UnidentifiedImageError, OSError, ValueError,
            Image.DecompressionBombError):
        raise HTTPException(
            status_code=400,
            detail="Invalid or unsupported image"
        )
