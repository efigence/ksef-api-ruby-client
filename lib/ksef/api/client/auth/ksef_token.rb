require "active_support/inflector"
require "net/http"
require "json"

class Ksef::Api::Client::Auth::KsefToken
  class Error < StandardError; end
  IDENTIFIER_TYPES = %w[nip internal_id nip_vat_ue peppol_id].freeze

  def initialize(ksef_token, identifier, identifier_type)
    @ksef_token = ksef_token
    @identifier = identifier
    @identifier_type = identifier_type.to_s
  end

  def access_token
    validate_settings!

    challenge = fetch_challenge
    encrypted = encrypt(@ksef_token, challenge["timestamp"])
  end

  private

  def base_url
    Ksef::Api::Client.configuration.base_url
  end

  def fetch_challenge
    uri = URI("#{base_url}/auth/challenge")
    response = post_request(uri)

    data = JSON.parse(response.body)
    raise Error, "Failed to download challenge" if data["challenge"].nil? || data["challenge"].empty?

    data
  end

  def request_token(challenge, encrypted)
    body = {
      contextIdentifier: { type: @identifier_type.camelize, value: @identifier },
      challenge: challenge,
      encryptedToken: encrypted
    }

    uri = URI("#{base_url}/auth/ksef-token")
    response = post_request(uri, body.to_json)

    raise Error, "KsefToken download error: #{response.body}" if response.code.to_i >= 400

    JSON.parse(response.body)
  end

  def redeem_access_token(token)
    uri = URI("#{base_url}/auth/token/redeem")
    headers = json_headers.merge("Authorization" => "Bearer #{token}")
    response = post_request(uri, nil, headers)

    raise Error, "AccessToken download error: #{response.body}" if response.code.to_i >= 400

    JSON.parse(response.body).dig("accessToken", "token")
  end

  def post_request(uri, body = nil, headers = json_headers)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == 'https')

    request = Net::HTTP::Post.new(uri.request_uri, headers)
    request.body = body if body

    http.request(request)
  end

  def encrypt(token, timestamp)
    KsefApi::Certs.encrypt_with_ksef_cert(token, timestamp)
  end

  def json_headers
    { 'Content-Type' => 'application/json', 'Accept' => 'application/json' }
  end

  def validate_settings!
    raise Error, "KSeF token is missing" if @ksef_token.nil? || @ksef_token.strip.empty?
    raise Error, "Identifier is missing" if @identifier.nil? || @identifier.strip.empty?
    raise Error, "Invalid identifier type" unless IDENTIFIER_TYPES.include?(@identifier_type)
  end
end
