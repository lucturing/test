class AddExpirationToCards < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :expiration, :string
  end
end
