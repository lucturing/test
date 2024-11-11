class AddEnvelopeAmountInCentsToTrans < ActiveRecord::Migration[7.0]
  def change
    add_column :trans, :envelope_amount_in_cents, :integer, null: false,
                                                            default: 0
  end
end
