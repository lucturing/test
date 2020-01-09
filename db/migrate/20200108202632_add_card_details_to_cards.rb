class AddCardDetailsToCards < ActiveRecord::Migration[6.0]
  def change
    add_column :cards, :pin_fail_count, :integer, default: 0, null: false
    add_column :cards, :pin_fail_date, :datetime
    add_column :cards, :freeze_info, :jsonb, default: {}, null: false
  end
end
