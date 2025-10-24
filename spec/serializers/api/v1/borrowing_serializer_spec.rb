# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::BorrowingSerializer do
  let(:user) do
    User.create!(
      email: 'user@example.com',
      password: 'password123',
      password_confirmation: 'password123',
      role: :member
    )
  end

  let(:book) do
    Book.create!(
      title: 'Test Book',
      author: 'Test Author',
      isbn: '9781234567890',
      total_copies: 5
    )
  end

  let(:borrowing) do
    Borrowing.create!(
      user: user,
      book: book
    )
  end

  let(:serializer) { described_class.new(borrowing) }
  let(:serialized_data) { serializer.serializable_hash }

  describe 'serialization' do
    it 'includes the expected keys in data' do
      expect(serialized_data[:data]).to have_key(:id)
      expect(serialized_data[:data]).to have_key(:type)
      expect(serialized_data[:data]).to have_key(:attributes)
    end

    it 'sets the correct type' do
      expect(serialized_data[:data][:type]).to eq(:borrowing)
    end

    it 'sets the correct id' do
      expect(serialized_data[:data][:id]).to eq(borrowing.id.to_s)
    end

    describe 'attributes' do
      let(:attributes) { serialized_data[:data][:attributes] }

      it 'includes all expected attributes' do
        expect(attributes).to have_key(:id)
        expect(attributes).to have_key(:user_id)
        expect(attributes).to have_key(:book_id)
        expect(attributes).to have_key(:due_date)
        expect(attributes).to have_key(:returned_at)
        expect(attributes).to have_key(:created_at)
        expect(attributes).to have_key(:updated_at)
      end

      it 'returns the correct user_id' do
        expect(attributes[:user_id]).to eq(user.id)
      end

      it 'returns the correct book_id' do
        expect(attributes[:book_id]).to eq(book.id)
      end

      it 'formats due_date as ISO8601' do
        expect(attributes[:due_date]).to eq(borrowing.due_date.iso8601)
      end

      it 'formats returned_at as ISO8601 when present' do
        borrowing.update!(returned_at: Time.current)
        serializer = described_class.new(borrowing)
        attributes = serializer.serializable_hash[:data][:attributes]
        expect(attributes[:returned_at]).to eq(borrowing.returned_at.iso8601)
      end

      it 'returns nil for returned_at when not returned' do
        expect(attributes[:returned_at]).to be_nil
      end

      it 'formats created_at as ISO8601' do
        expect(attributes[:created_at]).to eq(borrowing.created_at.iso8601)
      end

      it 'formats updated_at as ISO8601' do
        expect(attributes[:updated_at]).to eq(borrowing.updated_at.iso8601)
      end
    end

    describe 'relationships' do
      it 'includes book relationship' do
        expect(serialized_data[:data]).to have_key(:relationships)
        expect(serialized_data[:data][:relationships]).to have_key(:book)
      end

      it 'includes user relationship' do
        expect(serialized_data[:data][:relationships]).to have_key(:user)
      end
    end
  end

  describe 'collection serialization' do
    let(:borrowing2) do
      user2 = User.create!(
        email: 'user2@example.com',
        password: 'password123',
        password_confirmation: 'password123',
        role: :member
      )
      Borrowing.create!(user: user2, book: book)
    end

    let(:borrowings) { [ borrowing, borrowing2 ] }
    let(:serializer) { described_class.new(borrowings) }

    it 'serializes multiple borrowings' do
      expect(serialized_data[:data]).to be_an(Array)
      expect(serialized_data[:data].length).to eq(2)
    end

    it 'includes all borrowing attributes for each item' do
      serialized_data[:data].each do |item|
        expect(item[:attributes]).to have_key(:id)
        expect(item[:attributes]).to have_key(:user_id)
        expect(item[:attributes]).to have_key(:book_id)
        expect(item[:attributes]).to have_key(:due_date)
      end
    end
  end
end
