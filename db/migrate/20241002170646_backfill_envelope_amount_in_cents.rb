class BackfillEnvelopeAmountInCents < ActiveRecord::Migration[7.0]
  def change
    # Tran.where.not(subaccount_id: nil).update_all('envelope_amount_in_cents = amount_in_cents')
  end
end
