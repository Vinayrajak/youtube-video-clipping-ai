# PeakCut: one image with the web server, the clip pipeline and ffmpeg.
FROM python:3.11-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends ffmpeg ca-certificates bzip2 fonts-noto-core fonts-noto-cjk \
 && rm -rf /var/lib/apt/lists/*
# yt-dlp needs a JavaScript runtime for YouTube
COPY --from=denoland/deno:bin /deno /usr/local/bin/deno

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY studio studio
COPY web web

ENV PEAKCUT_DATA=/data \
    PEAKCUT_MODELS=/app/models \
    PEAKCUT_HOST=0.0.0.0 \
    PEAKCUT_PORT=8765 \
    PEAKCUT_TRUST_PROXY=1 \
    PEAKCUT_LOW_RAM=1 \
    PEAKCUT_JOB_WORKERS=1 \
    PEAKCUT_RENDER_WORKERS=1 \
    PEAKCUT_ASR_THREADS=1 \
    PEAKCUT_FFMPEG_THREADS=2 \
    PEAKCUT_LONG_VIDEO_SEC=60 \
    PEAKCUT_MIN_FREE_DISK_GB=0.05 \
    PEAKCUT_MIN_FREE_RAM_GB=0.1 \
    PEAKCUT_PUBLIC_URL=https://youtube-video-clipping-ai.netlify.app \
    PEAKCUT_ALLOWED_HOSTS=youtube-video-clipping-ai.netlify.app,youtube-video-clipping-ai-production.up.railway.app \
    PYTHONUNBUFFERED=1
RUN mkdir -p /data /app/models && python -m studio.fetch_model
EXPOSE 8765
HEALTHCHECK --interval=30s --timeout=5s --start-period=120s CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8765/healthz', timeout=4)"
# the first start downloads the speech model into /data/models by itself (about 480 MB)
CMD ["python", "-m", "studio.server"]
