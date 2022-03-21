class AddCardIdToTxes < ActiveRecord::Migration[6.1]
  def change
    add_reference :trans, :card
  end
end
