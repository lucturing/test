class CreateZetaTags < ActiveRecord::Migration[7.0]
  def change
    create_table :zeta_tags do |t|
      t.references :user, null: false, index: false
      t.string :name, null: false
      t.datetime :deleted_at, index: true

      t.timestamps
    end

    add_index :zeta_tags, %i[user_id], unique: true, where: 'deleted_at IS NULL'
    add_index :zeta_tags, 'lower((name)::text)', name: :index_zeta_tags_on_lower_name, unique: true
  end
end
