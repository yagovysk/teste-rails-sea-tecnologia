class CreateTickets < ActiveRecord::Migration[8.0]
  def change
    create_table :tickets do |t|
      t.string :title, null: false
      t.text :description, null: false
      t.integer :priority, null: false, default: 1
      t.integer :status, null: false, default: 0
      t.datetime :due_at
      t.datetime :closed_at
      t.references :customer, null: false, foreign_key: { to_table: :users }
      t.references :agent, null: true, foreign_key: { to_table: :users }

      t.timestamps
    end

    add_index :tickets, :status
    add_index :tickets, :priority
    add_index :tickets, :due_at
  end
end
