# frozen_string_literal: true

require "bcrypt"

# Service object for managing opaque API tokens
# Tokens are stored as UID (public identifier) + BCrypt digest for verification
# Format: "<uuid>:<random_token>"
class ApiToken
  API_TOKEN_LENGTH = 32
  API_TOKEN_TTL = 3.days

  # Generates a new raw token and persists its digest and uid.
  # Returns the raw token to be given to the client (store this only once).
  #
  # @param user [User] the user to generate a token for
  # @param expires_at [ActiveSupport::TimeWithZone] when the token should expire
  # @return [String] the raw token in format "<uid>:<raw>"
  def self.generate_for_user!(user, expires_at: API_TOKEN_TTL.from_now)
    raw = SecureRandom.urlsafe_base64(API_TOKEN_LENGTH)
    uid = SecureRandom.uuid
    digest = BCrypt::Password.create(raw)

    user.update!(
      api_token_uid: uid,
      api_token_digest: digest,
      api_token_expires_at: expires_at
    )

    "#{uid}:#{raw}"
  end

  # Validates a token in the format "<uid>:<raw>" and returns the user if valid.
  # Returns nil if token is invalid, expired, or user not found.
  #
  # @param token [String] the raw token in format "<uid>:<raw>"
  # @return [User, nil] the authenticated user or nil
  def self.find_user(token)
    return nil if token.blank? || !token.include?(":")

    uid, raw = token.split(":", 2)
    return nil if uid.blank? || raw.blank?

    user = User.find_by(api_token_uid: uid)
    return nil unless user&.api_token_digest.present?
    return nil if token_expired?(user)

    verify_token(user.api_token_digest, raw) ? user : nil
  end

  # Clears the stored token for a user (effectively logging them out)
  #
  # @param user [User] the user to clear the token for
  # @return [Boolean] whether the update succeeded
  def self.clear_for_user!(user)
    user.update!(
      api_token_uid: nil,
      api_token_digest: nil,
      api_token_expires_at: nil
    )
  end

  # Private helper methods
  class << self
    private

    def token_expired?(user)
      user.api_token_expires_at.present? && user.api_token_expires_at < Time.current
    end

    def verify_token(digest, raw_token)
      BCrypt::Password.new(digest) == raw_token
    rescue BCrypt::Errors::InvalidHash
      false
    end
  end
end
