class ApiProxyController < ApplicationController
  skip_before_action :verify_authenticity_token

  def proxy
    path = params[:path]

    if path == "listings/cities"
      proxy_to_external_api(path)
    elsif path == "listings"
      proxy_listings_with_params
    else
      render json: { error: "Endpoint not supported" }, status: :not_found
    end
  end

  private

  def proxy_to_external_api(path)
    access_token = get_access_token

    unless access_token
      return render json: { error: "Failed to authenticate with external API" }, status: :unauthorized
    end

    base_url = ENV['API_URL']
    url = "#{base_url}/#{path}"

    begin
      response = Faraday.get(url) do |req|
        req.headers['Content-Type'] = 'application/json'
        req.headers['Accept'] = 'application/json'
        req.headers['Authorization'] = "Bearer #{access_token}"
      end

      if response.success?
        render json: JSON.parse(response.body), status: response.status
      else
        render json: { error: "External API error: #{response.status}" }, status: response.status
      end
    rescue Faraday::Error => e
      render json: { error: "Connection error: #{e.message}" }, status: :bad_gateway
    rescue JSON::ParserError => e
      render json: { error: "Invalid response from external API" }, status: :bad_gateway
    end
  end

  def proxy_listings_with_params
    access_token = get_access_token

    unless access_token
      return render json: { error: "Failed to authenticate with external API" }, status: :unauthorized
    end

    base_url = ENV['API_URL']
    url = "#{base_url}/listings"

    # Build query parameters from all params except Rails-specific ones
    query_params = request.query_parameters.except(:controller, :action, :path)

    begin
      response = Faraday.get(url) do |req|
        req.headers['Content-Type'] = 'application/json'
        req.headers['Accept'] = 'application/json'
        req.headers['Authorization'] = "Bearer #{access_token}"
        req.params = query_params if query_params.any?
      end

      if response.success?
        render json: JSON.parse(response.body), status: response.status
      else
        render json: { error: "External API error: #{response.status}" }, status: response.status
      end
    rescue Faraday::Error => e
      render json: { error: "Connection error: #{e.message}" }, status: :bad_gateway
    rescue JSON::ParserError => e
      render json: { error: "Invalid response from external API" }, status: :bad_gateway
    end
  end

  def get_access_token
    # Check if we have a valid cached token
    cached_token = Rails.cache.read('boomnow_access_token')
    return cached_token if cached_token

    # Get new token
    client_id = ENV['API_CLIENT_ID']
    client_secret = ENV['API_CLIENT_SECRET']
    token_url = "https://app.boomnow.com/open_api/v1/auth/token"

    begin
      response = Faraday.post(token_url) do |req|
        req.headers['Content-Type'] = 'application/json'
        req.headers['Accept'] = 'application/json'
        req.body = {
          client_id: client_id,
          client_secret: client_secret
        }.to_json
      end

      if response.success?
        token_data = JSON.parse(response.body)
        access_token = token_data['access_token']
        expires_in = token_data['expires_in'] || 3600 # Default to 1 hour if not provided

        # Cache the token with expiration time (minus 60 seconds buffer)
        Rails.cache.write('boomnow_access_token', access_token, expires_in: expires_in - 60)

        access_token
      else
        Rails.logger.error "Failed to get access token: #{response.status} - #{response.body}"
        nil
      end
    rescue Faraday::Error => e
      Rails.logger.error "Connection error getting access token: #{e.message}"
      nil
    rescue JSON::ParserError => e
      Rails.logger.error "Invalid response when getting access token: #{e.message}"
      nil
    end
  end
end