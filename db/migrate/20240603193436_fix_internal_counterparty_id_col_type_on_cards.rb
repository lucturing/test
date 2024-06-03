class FixInternalCounterpartyIdColTypeOnCards < ActiveRecord::Migration[7.0]
  def change
    change_column :cards, :internal_counterparty_id, :bigint, using: 'internal_counterparty_id::bigint'
  end
end
