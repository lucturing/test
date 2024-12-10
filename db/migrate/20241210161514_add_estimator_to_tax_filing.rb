class AddEstimatorToTaxFiling < ActiveRecord::Migration[7.0]
  def change
    add_column :tax_filings, :estimator_amount_in_cents, :integer
    add_column :tax_filings, :estimator_updated_at, :datetime
    add_column :tax_filings,
               :estimator_status,
               :string,
               null: false,
               default: 'NOT_STARTED'
  end
end
