import json


def lambda_handler(event, context):
    """Responde com uma saudação em JSON.

    Rota: GET /hello (API Gateway HTTP API).
    """
    nome = "Mauro"
    if event and event.get("queryStringParameters"):
        nome = event["queryStringParameters"].get("nome", nome)

    return {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(
            {
                "mensagem": f"Ola, {nome}! Esta resposta veio de uma Lambda na AWS.",
                "projeto": "serverless-lambda-api",
                "tecnologia": "Terraform + AWS Lambda + API Gateway",
            },
            ensure_ascii=False,
        ),
    }
