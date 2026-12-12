import boto3

s3 = boto3.client("s3")
BUCKET_NAME = "nexacloud-error-page-bucket-186753"
KEY = "error.html"


def lambda_handler(event, context):
    try:
        response = s3.get_object(Bucket=BUCKET_NAME, Key=KEY)
        html_content = response["Body"].read().decode("utf-8")
        return {
            "isBase64Encoded": False,
            "statusCode": 503,
            "statusDescription": "503 Service Unavailable",
            "headers": {"Content-Type": "text/html; charset=utf-8"},
            "body": html_content,
        }
    except Exception as e:
        return {
            "isBase64Encoded": False,
            "statusCode": 503,
            "statusDescription": "503 Service Unavailable",
            "headers": {"Content-Type": "text/html; charset=utf-8"},
            "body": f"<h1>Error al obtener la pagina estatica</h1><p>{str(e)}</p>",
        }
