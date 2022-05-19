class UpdateCardIdColumnNameOnTrans < ActiveRecord::Migration[6.1]
  def change
    rename_column :trans, :temp_card_id, :tp_card_id
  end
end
