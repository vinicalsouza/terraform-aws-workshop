output "api_url" {
  description = "URL base da API HTTP."
  value       = aws_apigatewayv2_api.hello.api_endpoint
}

output "hello_url" {
  description = "URL completa da rota GET /hello."
  value       = "${aws_apigatewayv2_api.hello.api_endpoint}/hello"
}

output "lambda_function_name" {
  description = "Nome da função Lambda criada."
  value       = aws_lambda_function.hello.function_name
}
