# Simulasi "VM Linux kustom" - pakai base image OS penuh, BUKAN slim/alpine,
# supaya mendekati pengalaman provisioning VM (banyak tool tersedia).
FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# Tool untuk skenario backup terjadwal: cron (penjadwal), rsync (salin file), curl (utilitas)
RUN apt-get update && apt-get install -y cron rsync curl && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/provision

COPY provision.sh .
# sed menghapus CRLF jika file dibuat di Windows
RUN sed -i 's/\r$//' provision.sh && chmod +x provision.sh

# Simulasi user-data script EC2: provisioning jalan otomatis saat container start
ENTRYPOINT ["./provision.sh"]