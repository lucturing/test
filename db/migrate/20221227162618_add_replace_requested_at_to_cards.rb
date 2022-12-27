class AddReplaceRequestedAtToCards < ActiveRecord::Migration[6.1]
  def change
    add_column :cards, :replacement_requested_at, :datetime
  end
end
