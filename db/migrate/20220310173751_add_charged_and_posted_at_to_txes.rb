class AddChargedAndPostedAtToTxes < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :charged_at, :datetime, index: true
    add_column :trans, :posted_at, :datetime, index: true
  end
end
