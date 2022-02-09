class CreateAffiliates < ActiveRecord::Migration[6.1]
  def change
    create_table :affiliates do |t|
      t.string :name, null: false
      t.string :default_slug

      t.timestamps
    end
  end
end
