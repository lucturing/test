class AddUniquenessConstraintToDigitalWalletTokenExternalId < ActiveRecord::Migration[7.0]
  def change
    dupes = DigitalWalletToken.group(:external_id).count.filter {|k, v| (v || 0) > 1}
    if dupes.any?
      dupes.each do |external_id, count|
        DigitalWalletToken.where(external_id: external_id).order(created_at: :desc).offset(1).destroy_all
      end
    end

    add_index :digital_wallet_tokens, :external_id, unique: true
  end
end
