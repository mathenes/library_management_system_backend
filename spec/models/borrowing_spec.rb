# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Borrowing, type: :model do
  let(:user) do
    User.create!(
      email: 'user@example.com',
      password: 'password123',
      password_confirmation: 'password123',
      role: :member
    )
  end
  let(:book) { Book.create!(title: 'Test Book', author: 'Test Author', isbn: '9780123456789', total_copies: 3) }

  describe 'associations' do
    it { should belong_to(:user) }
    it { should belong_to(:book) }
  end

  describe 'validations' do
    context 'when book is available' do
      it 'is valid with valid attributes' do
        borrowing = Borrowing.new(user: user, book: book)
        expect(borrowing).to be_valid
      end
    end

    context 'when book has no copies available' do
      let(:book_no_copies) do
        Book.create!(
          title: 'Unavailable Book',
          author: 'Test Author',
          isbn: '9780987654321',
          total_copies: 0
        )
      end

      it 'is invalid' do
        borrowing = Borrowing.new(user: user, book: book_no_copies)
        expect(borrowing).not_to be_valid
      end

      it 'adds an error to book attribute' do
        borrowing = Borrowing.new(user: user, book: book_no_copies)
        borrowing.valid?
        expect(borrowing.errors[:book]).to include('is not available for borrowing (no copies available)')
      end

      it 'does not save the borrowing' do
        borrowing = Borrowing.new(user: user, book: book_no_copies)
        expect(borrowing.save).to be false
      end

      it 'does not create a borrowing record' do
        expect {
          Borrowing.create(user: user, book: book_no_copies)
        }.not_to change(Borrowing, :count)
      end
    end
  end

  describe 'callbacks' do
    describe '#set_due_date' do
      it 'sets due_date to 14 days from creation' do
        borrowing = Borrowing.create!(user: user, book: book)
        expect(borrowing.due_date).to be > Time.current + 13.days
        expect(borrowing.due_date).to be < Time.current + 15.days
      end

      it 'uses the DefaultBorrowingPeriod constant' do
        expect(Borrowing::DefaultBorrowingPeriod).to eq(14.days)
      end
    end

    describe '#decrement_book_copies' do
      it 'decrements book total_copies after creating borrowing' do
        expect {
          Borrowing.create!(user: user, book: book)
        }.to change { book.reload.total_copies }.from(3).to(2)
      end

      it 'decrements by exactly 1' do
        initial_copies = book.total_copies
        Borrowing.create!(user: user, book: book)
        expect(book.reload.total_copies).to eq(initial_copies - 1)
      end

      context 'when multiple borrowings are created' do
        it 'decrements for each borrowing' do
          user2 = User.create!(email: 'user2@example.com', password: 'password', password_confirmation: 'password', role: :member)
          user3 = User.create!(email: 'user3@example.com', password: 'password', password_confirmation: 'password', role: :member)

          expect {
            Borrowing.create!(user: user, book: book)
            Borrowing.create!(user: user2, book: book)
            Borrowing.create!(user: user3, book: book)
          }.to change { book.reload.total_copies }.from(3).to(0)
        end
      end

      context 'when database constraint would be violated' do
        let(:last_copy_book) do
          Book.create!(
            title: 'Last Copy Book',
            author: 'Test Author',
            isbn: '9781111111111',
            total_copies: 1
          )
        end

        it 'prevents borrowing beyond available copies' do
          Borrowing.create!(user: user, book: last_copy_book)

          borrowing2 = Borrowing.new(user: user, book: last_copy_book)
          expect(borrowing2.save).to be false
        end

        it 'does not create the second borrowing' do
          Borrowing.create!(user: user, book: last_copy_book)

          expect {
            Borrowing.create(user: user, book: last_copy_book)
          }.not_to change(Borrowing, :count)
        end

        it 'keeps total_copies at 0 (not negative)' do
          Borrowing.create!(user: user, book: last_copy_book)
          Borrowing.create(user: user, book: last_copy_book)

          expect(last_copy_book.reload.total_copies).to eq(0)
        end
      end
    end
  end

  describe 'borrowing workflow' do
    it 'creates a complete borrowing record' do
      borrowing = Borrowing.create!(user: user, book: book)

      expect(borrowing.user).to eq(user)
      expect(borrowing.book).to eq(book)
      expect(borrowing.due_date).to be_present
      expect(borrowing.returned_at).to be_nil
      expect(borrowing.created_at).to be_present
      expect(borrowing.updated_at).to be_present
    end

    it 'persists the borrowing to the database' do
      borrowing = Borrowing.create!(user: user, book: book)
      persisted_borrowing = Borrowing.find(borrowing.id)

      expect(persisted_borrowing.user_id).to eq(user.id)
      expect(persisted_borrowing.book_id).to eq(book.id)
    end
  end

  describe 'concurrent borrowing scenario' do
    let(:popular_book) do
      Book.create!(
        title: 'Popular Book',
        author: 'Famous Author',
        isbn: '9782222222222',
        total_copies: 1
      )
    end
    let(:user2) do
      User.create!(
        email: 'user2@example.com',
        password: 'password123',
        password_confirmation: 'password123',
        role: :member
      )
    end

    it 'handles race condition with database constraint' do
      # First borrowing succeeds
      borrowing1 = Borrowing.create!(user: user, book: popular_book)
      expect(borrowing1).to be_persisted
      expect(popular_book.reload.total_copies).to eq(0)

      # Second borrowing should fail validation
      borrowing2 = Borrowing.new(user: user2, book: popular_book)
      expect(borrowing2).not_to be_valid
      expect(borrowing2.save).to be false
      expect(popular_book.reload.total_copies).to eq(0)
    end
  end

  describe 'edge cases' do
    context 'when book is nil' do
      it 'does not raise an error during validation' do
        borrowing = Borrowing.new(user: user, book: nil)
        expect { borrowing.valid? }.not_to raise_error
      end
    end

    context 'when user borrows multiple different books' do
      let(:book2) { Book.create!(title: 'Book 2', author: 'Author 2', isbn: '9783333333333', total_copies: 2) }
      let(:book3) { Book.create!(title: 'Book 3', author: 'Author 3', isbn: '9784444444444', total_copies: 2) }

      it 'allows multiple borrowings for different books' do
        borrowing1 = Borrowing.create!(user: user, book: book)
        borrowing2 = Borrowing.create!(user: user, book: book2)
        borrowing3 = Borrowing.create!(user: user, book: book3)

        expect(borrowing1).to be_persisted
        expect(borrowing2).to be_persisted
        expect(borrowing3).to be_persisted
        expect(user.borrowings.count).to eq(3)
      end

      it 'decrements each book correctly' do
        Borrowing.create!(user: user, book: book)
        Borrowing.create!(user: user, book: book2)
        Borrowing.create!(user: user, book: book3)

        expect(book.reload.total_copies).to eq(2)
        expect(book2.reload.total_copies).to eq(1)
        expect(book3.reload.total_copies).to eq(1)
      end
    end

    context 'when multiple users borrow the same book' do
      let(:user2) do
        User.create!(
          email: 'user2@example.com',
          password: 'password123',
          password_confirmation: 'password123',
          role: :member
        )
      end
      let(:user3) do
        User.create!(
          email: 'user3@example.com',
          password: 'password123',
          password_confirmation: 'password123',
          role: :member
        )
      end

      it 'allows multiple users to borrow copies' do
        borrowing1 = Borrowing.create!(user: user, book: book)
        borrowing2 = Borrowing.create!(user: user2, book: book)
        borrowing3 = Borrowing.create!(user: user3, book: book)

        expect(borrowing1).to be_persisted
        expect(borrowing2).to be_persisted
        expect(borrowing3).to be_persisted
        expect(book.reload.total_copies).to eq(0)
      end
    end

    context 'when user tries to borrow the same book twice' do
      it 'prevents duplicate active borrowings' do
        Borrowing.create!(user: user, book: book)

        duplicate_borrowing = Borrowing.new(user: user, book: book)
        expect(duplicate_borrowing).not_to be_valid
        expect(duplicate_borrowing.errors[:base]).to include("You have already borrowed this book and haven't returned it yet")
      end

      it 'does not decrement book copies for invalid borrowing' do
        Borrowing.create!(user: user, book: book)
        initial_copies = book.reload.total_copies

        expect {
          Borrowing.create(user: user, book: book)
        }.not_to change { book.reload.total_copies }.from(initial_copies)
      end

      it 'allows borrowing again after returning the book' do
        borrowing = Borrowing.create!(user: user, book: book)
        borrowing.update!(returned_at: Time.current)

        new_borrowing = Borrowing.new(user: user, book: book)
        expect(new_borrowing).to be_valid
      end
    end
  end

  describe 'database constraint protection' do
    it 'has a check constraint on books.total_copies' do
      book.update!(total_copies: 0)

      expect {
        ActiveRecord::Base.connection.execute(
          "UPDATE books SET total_copies = -1 WHERE id = #{book.id}"
        )
      }.to raise_error(ActiveRecord::StatementInvalid, /books_total_copies_check/)
    end

    it 'prevents total_copies from going negative via decrement' do
      book.update!(total_copies: 0)

      expect {
        book.decrement!(:total_copies)
      }.to raise_error(ActiveRecord::StatementInvalid, /books_total_copies_check/)
    end
  end
end
