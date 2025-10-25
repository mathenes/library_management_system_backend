class Book < ApplicationRecord
  # Associations
  has_many :borrowings, dependent: :destroy

  # Validations
  validates :title, presence: true, length: { maximum: 255 }
  validates :author, presence: true, length: { maximum: 100 }
  validates :genre, length: { maximum: 50 }, allow_blank: true
  validates :isbn, presence: true,
                   uniqueness: { case_sensitive: false },
                   length: { maximum: 17 },
                   format: {
                     with: /\A(?:\d{9}[\dX]|\d{13})\z/,
                     message: "must be a valid ISBN-10 or ISBN-13 format"
                   }
  validates :total_copies, presence: true,
                           numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  # Callbacks
  before_validation :normalize_isbn
  before_destroy :check_if_borrowed, prepend: true

  # Scopes
  scope :search, ->(query) {
    return all if query.blank?

    where(
      "LOWER(title) LIKE :query OR LOWER(author) LIKE :query OR LOWER(genre) LIKE :query",
      query: "%#{query.downcase}%"
    )
  }


  private

  def normalize_isbn
    self.isbn = isbn.to_s.gsub(/[^0-9X]/i, "").upcase if isbn.present?
  end

  def check_if_borrowed
    return unless borrowings.active.exists?

    errors.add(:borrowings, "book cannot be deleted (it's currently borrowed)")
    throw :abort
  end
end
