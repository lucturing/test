class CreateProductTests < ActiveRecord::Migration[6.1]
  def change
    create_table :product_tests do |t|
      t.string :assignment_method
      t.date :starts_on
      t.date :ends_on
      t.string :name
      t.string :description
      t.text :variants, array: true, default: []

      t.timestamps
    end
  end
end
