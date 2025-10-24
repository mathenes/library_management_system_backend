class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  enum :role, { member: 0, librarian: 1 }, default: :member

  # Associations
  has_many :borrowings, dependent: :destroy

  validates :password_confirmation, presence: true, on: :create

  # API Token methods - delegates to ApiToken service
  def generate_api_token!(expires_at: ApiToken::API_TOKEN_TTL.from_now)
    ApiToken.generate_for_user!(self, expires_at: expires_at)
  end

  def clear_api_token!
    ApiToken.clear_for_user!(self)
  end

  def api_token_valid?
    api_token_uid.present? &&
      api_token_digest.present? &&
      (api_token_expires_at.nil? || api_token_expires_at > Time.current)
  end
end
