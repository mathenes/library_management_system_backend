class AddApiTokensToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :api_token_uid, :string
    add_column :users, :api_token_digest, :string
    add_column :users, :api_token_expires_at, :datetime
    add_index :users, :api_token_uid, unique: true
  end
end
