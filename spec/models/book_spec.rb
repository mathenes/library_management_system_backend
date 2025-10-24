require 'rails_helper'

RSpec.describe Book, type: :model do
  subject(:book) { described_class.new(valid_attributes) }

  let(:valid_attributes) do
    {
      title: 'The Great Gatsby',
      author: 'F. Scott Fitzgerald',
      genre: 'Fiction',
      isbn: '9780743273565',
      total_copies: 5
    }
  end
  describe 'validations' do
    it { should have_many(:borrowings) }
    it { should validate_presence_of(:title) }
    it { should validate_length_of(:title).is_at_most(255) }

    it { should validate_presence_of(:author) }
    it { should validate_length_of(:author).is_at_most(100) }

    it { should validate_length_of(:genre).is_at_most(50) }
    it { should allow_value(nil).for(:genre) }
    it { should allow_value('').for(:genre) }

    it { should validate_presence_of(:isbn) }
    it { should validate_uniqueness_of(:isbn).case_insensitive }
    it { should validate_length_of(:isbn).is_at_most(17) }

    it { should validate_presence_of(:total_copies) }
    it { should validate_numericality_of(:total_copies).only_integer.is_greater_than_or_equal_to(0) }

    describe 'isbn format validation' do
      it 'is valid with a valid ISBN-13' do
        book.isbn = '9780743273565'
        expect(book).to be_valid
      end

      it 'is valid with a valid ISBN-10' do
        book.isbn = '0743273565'
        expect(book).to be_valid
      end

      it 'is valid with ISBN containing hyphens (normalized)' do
        book.isbn = '978-0-7432-7356-5'
        expect(book).to be_valid
        expect(book.isbn).to eq('9780743273565')
      end

      it 'is valid with ISBN containing spaces (normalized)' do
        book.isbn = '978 0 7432 7356 5'
        expect(book).to be_valid
        expect(book.isbn).to eq('9780743273565')
      end

      it 'converts isbn to uppercase (for ISBN-10 with X)' do
        book.isbn = '043942089x'
        expect(book).to be_valid
        expect(book.isbn).to eq('043942089X')
      end

      it 'is invalid with an invalid format' do
        book.isbn = 'invalid-isbn'
        expect(book).not_to be_valid
        expect(book.errors[:isbn]).to include('must be a valid ISBN-10 or ISBN-13 format')
      end
    end
  end

  describe 'callbacks' do
    describe '#normalize_isbn' do
      it 'removes hyphens from ISBN before validation' do
        book = described_class.new(
          title: 'Test Book',
          author: 'Test Author',
          isbn: '978-0-7432-7356-5',
          total_copies: 1
        )

        book.valid?
        expect(book.isbn).to eq('9780743273565')
      end

      it 'removes spaces from ISBN before validation' do
        book = described_class.new(
          title: 'Test Book',
          author: 'Test Author',
          isbn: '978 0 7432 7356 5',
          total_copies: 1
        )

        book.valid?
        expect(book.isbn).to eq('9780743273565')
      end

      it 'handles nil isbn gracefully' do
        book = described_class.new(
          title: 'Test Book',
          author: 'Test Author',
          isbn: nil,
          total_copies: 1
        )

        expect { book.valid? }.not_to raise_error
      end
    end

    describe '#check_if_borrowed' do
      let(:user) { User.create!(email: 'test@example.com', password: 'password123', password_confirmation: 'password123', role: 'member') }
      let!(:book) { described_class.create!(valid_attributes) }

      context 'when the book has active borrowings' do
        before do
          Borrowing.create!(
            user: user,
            book: book,
          )
        end

        it 'prevents deletion of the book' do
          expect(book.destroy).to be_falsey
        end

        it 'adds an error to the book' do
          book.destroy
          expect(book.errors[:borrowings]).to include("book cannot be deleted (it's currently borrowed)")
        end

        it 'does not delete the book from the database' do
          expect {
            book.destroy
          }.not_to change(described_class, :count)
        end
      end

      context 'when the book has no active borrowings' do
        it 'allows deletion of the book' do
          expect(book.destroy).to be_truthy
        end

        it 'deletes the book from the database' do
          expect {
            book.destroy
          }.to change(described_class, :count).by(-1)
        end
      end

      context 'when the book has returned borrowings' do
        before do
          Borrowing.create!(
            user: user,
            book: book,
            due_date: 14.days.from_now,
            returned_at: Time.current
          )
        end

        it 'allows deletion of the book' do
          expect(book.destroy).to be_truthy
        end

        it 'deletes the book from the database' do
          expect {
            book.destroy
          }.to change(described_class, :count).by(-1)
        end
      end

      context 'when the book has multiple borrowings (some active, some returned)' do
        before do
          # Create an active borrowing
          Borrowing.create!(
            user: user,
            book: book,
            due_date: 14.days.from_now
          )

          # Create a returned borrowing
          another_user = User.create!(email: 'another@example.com', password: 'password123', password_confirmation: 'password123', role: 'member')
          Borrowing.create!(
            user: another_user,
            book: book,
            due_date: 14.days.from_now,
            returned_at: Time.current
          )
        end

        it 'prevents deletion of the book' do
          expect(book.destroy).to be_falsey
        end

        it 'adds an error to the book' do
          book.destroy
          expect(book.errors[:borrowings]).to include("book cannot be deleted (it's currently borrowed)")
        end
      end
    end
  end

  describe 'database constraints' do
    it 'has a default value of 1 for total_copies' do
      book = described_class.new(
        title: 'Test Book',
        author: 'Test Author',
        isbn: '1234567890'
      )
      book.save!
      expect(book.reload.total_copies).to eq(1)
    end

    it 'enforces isbn uniqueness at database level' do
      subject.save
      expect {
        described_class.create!(valid_attributes)
      }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end
end
