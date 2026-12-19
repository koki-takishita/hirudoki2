class CreateSubscriptions < ActiveRecord::Migration[8.1]
  def change
    create_table :subscriptions do |t|
      t.references :user, null: false, foreign_key: true
      t.integer :day_of_week, null: false
      t.string :bento_type, null: false
      t.integer :quantity, null: false
      t.references :delivery_area, null: false, foreign_key: true
      t.string :delivery_address, null: false
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :subscriptions, %i[user_id day_of_week], unique: true
    add_check_constraint :subscriptions, "quantity BETWEEN 1 AND 3", name: "subscriptions_quantity_range"
  end
end
