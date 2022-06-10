class AddConfidenceScoresToPlaidIdentityOwners < ActiveRecord::Migration[6.1]
  def change
    add_column :plaid_identity_owners, :confidence_scores, :jsonb, null: false, default: {}
  end
end
