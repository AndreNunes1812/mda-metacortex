FROM python:3.12-alpine
ENV PYTHONDONTWRITEBYTECODE=1
RUN adduser -D -u 10001 app
WORKDIR /home/app
COPY bomb.py /home/app/bomb.py
USER 10001
EXPOSE 5000
CMD ["python", "-u", "/home/app/bomb.py"]
