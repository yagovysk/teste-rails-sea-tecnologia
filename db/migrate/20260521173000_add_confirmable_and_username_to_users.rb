class AddConfirmableAndUsernameToUsers < ActiveRecord::Migration[8.0]
  class MigrationUser < ApplicationRecord
    self.table_name = "users"
  end

  def up
    add_column :users, :username, :string
    add_column :users, :confirmation_token, :string
    add_column :users, :confirmed_at, :datetime
    add_column :users, :confirmation_sent_at, :datetime
    add_column :users, :unconfirmed_email, :string

    add_index :users, :username, unique: true
    add_index :users, :confirmation_token, unique: true

    MigrationUser.reset_column_information
    now = Time.current

    MigrationUser.find_each do |user|
      base = user.email.to_s.split("@").first.downcase.gsub(/[^a-z0-9_.]/, "_")
      base = "user" if base.blank?

      candidate = base
      suffix = 1

      while MigrationUser.where.not(id: user.id).exists?(username: candidate)
        suffix += 1
        candidate = "#{base}_#{suffix}"
      end

      user.update_columns(
        username: candidate,
        confirmed_at: user.confirmed_at || now,
        confirmation_sent_at: user.confirmation_sent_at || now
      )
    end

    change_column_null :users, :username, false
  end

  def down
    remove_index :users, :confirmation_token
    remove_index :users, :username

    remove_column :users, :unconfirmed_email
    remove_column :users, :confirmation_sent_at
    remove_column :users, :confirmed_at
    remove_column :users, :confirmation_token
    remove_column :users, :username
  end
end
