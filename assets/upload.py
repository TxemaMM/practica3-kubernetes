"""Crea el bucket de MinIO y sube las imágenes iniciales. Se puede repetir sin problema."""
import os
from pathlib import Path

from minio import Minio

client = Minio(
    os.environ["MINIO_ENDPOINT"],
    access_key=os.environ["MINIO_ACCESS_KEY"],
    secret_key=os.environ["MINIO_SECRET_KEY"],
    secure=False,  # red interna del clúster
)
bucket = os.environ.get("MINIO_BUCKET", "game-images")

if not client.bucket_exists(bucket):
    client.make_bucket(bucket)

for image in sorted(Path(__file__).parent.glob("*.jpg")):
    client.fput_object(bucket, image.name, str(image), content_type="image/jpeg")
    print("Subida:", image.name)
