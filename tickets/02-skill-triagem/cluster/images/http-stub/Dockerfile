FROM python:3.12-alpine
ENV PYTHONDONTWRITEBYTECODE=1
RUN adduser -D -u 10001 app
WORKDIR /home/app
COPY server.py /home/app/server.py
USER 10001
EXPOSE 8080
CMD ["python", "-u", "/home/app/server.py"]
