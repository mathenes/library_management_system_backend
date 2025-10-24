# frozen_string_literal: true

module ApiHelpers
  def json_response
    @json_response ||= JSON.parse(response.body)
  end

  def auth_cookie
    response.cookies['api_token']
  end

  # JSON:API helpers for cleaner test code
  def json_data
    json_response['data']
  end

  def json_attributes
    json_data['attributes']
  end

  def json_type
    json_data['type']
  end

  def json_id
    json_data['id']
  end
end

RSpec.configure do |config|
  config.include ApiHelpers, type: :request
end
