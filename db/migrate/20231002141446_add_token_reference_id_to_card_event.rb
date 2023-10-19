class AddTokenReferenceIdToCardEvent < ActiveRecord::Migration[7.0]
  def change
    add_column :card_events, :token_reference_id, :string
    add_column :card_events, :token_requestor_name, :string
    add_column :card_events, :token_requestor_id, :string

    add_index :card_events, :token_reference_id
  end
end
