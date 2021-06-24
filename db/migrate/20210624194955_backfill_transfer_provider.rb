class BackfillTransferProvider < ActiveRecord::Migration[6.1]
  def change
    Transfer
      .where(from_type: 'Counterparty')
      .or(Transfer.where(to_type: 'Counterparty'))
      .update_all(provider: 'ach')
    Transfer
      .where(from_type: 'Goal')
      .or(Transfer.where(to_type: 'Goal'))
      .update_all(provider: 'zeta_book')
  end
end
