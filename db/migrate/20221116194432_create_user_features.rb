class CreateUserFeatures < ActiveRecord::Migration[6.1]
  def change
    create_table :user_features do |t|
      t.string :name
      t.string :description

      t.timestamps null: false
    end
    add_index :user_features, :name, unique: true
  end
end
