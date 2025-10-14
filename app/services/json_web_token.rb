# JWT Service for encoding and decoding JSON Web Tokens
# This is similar to Laravel's JWT packages (like tymon/jwt-auth)
#
# Usage:
#   token = JsonWebToken.encode(user_id: user.id)
#   decoded = JsonWebToken.decode(token)
#
# Configuration:
#   Development: Set JWT_SECRET_KEY in .env file (optional, will use credentials or secret_key_base)
#   Production: Set credentials.production.jwt.secret_key via: EDITOR="code --wait" rails credentials:edit

class JsonWebToken
  # Secret key to encode/decode tokens
  # Development: Uses .env file (JWT_SECRET_KEY) or credentials
  # Production: Uses Rails encrypted credentials
  #
  # Priority:
  #   Production:
  #     1. credentials.production.jwt.secret_key
  #     2. credentials.jwt.secret_key
  #     3. Fallback to secret_key_base
  #   Development/Test:
  #     1. ENV['JWT_SECRET_KEY'] from .env file
  #     2. credentials.jwt.secret_key
  #     3. Fallback to secret_key_base
  SECRET_KEY = if Rails.env.production?
    Rails.application.credentials.dig(:production, :jwt, :secret_key) ||
      Rails.application.credentials.dig(:jwt, :secret_key) ||
      Rails.application.secret_key_base
  else
    ENV["JWT_SECRET_KEY"] ||
      Rails.application.credentials.dig(:jwt, :secret_key) ||
      Rails.application.secret_key_base
  end

  # Encode a payload into a JWT token
  # @param payload [Hash] Data to encode in the token (e.g., { user_id: 1 })
  # @param exp [Integer] Token expiration time in hours (default: 24 hours)
  # @return [String] JWT token
  def self.encode(payload, exp = 24.hours.from_now)
    # Add expiration time to payload
    payload[:exp] = exp.to_i

    # Encode the payload using HS256 algorithm
    JWT.encode(payload, SECRET_KEY, "HS256")
  end

  # Decode a JWT token
  # @param token [String] JWT token to decode
  # @return [Hash] Decoded payload
  # @raise [JWT::DecodeError] If token is invalid or expired
  def self.decode(token)
    # Decode the token and return the payload
    body = JWT.decode(token, SECRET_KEY, true, { algorithm: "HS256" })[0]
    HashWithIndifferentAccess.new(body)
  rescue JWT::ExpiredSignature
    # Token has expired
    nil
  rescue JWT::DecodeError
    # Token is invalid
    nil
  end
end
