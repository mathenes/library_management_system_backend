# frozen_string_literal: true

module Api
  module V1
    class UserSerializer
      include JSONAPI::Serializer

      set_type :user
      set_id :id

      # Conditional proc for admin view
      DETAILED_VIEW = proc { |_record, params| params && params[:view] == :detailed }

      # Default attributes
      attributes :id, :email, :role

      # Conditional attributes for admin view
      attribute :created_at, if: DETAILED_VIEW do |user|
        user.created_at&.iso8601
      end

      attribute :updated_at, if: DETAILED_VIEW do |user|
        user.updated_at&.iso8601
      end

      attribute :api_token_expires_at, if: DETAILED_VIEW do |user|
        user.api_token_expires_at&.iso8601
      end
    end
  end
end
