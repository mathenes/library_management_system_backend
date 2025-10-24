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

  private

  def normalize_isbn
    self.isbn = isbn.to_s.gsub(/[^0-9X]/i, "").upcase if isbn.present?
  end
end
