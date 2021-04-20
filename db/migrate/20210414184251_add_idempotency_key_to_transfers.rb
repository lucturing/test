class AddIdempotencyKeyToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :idempotency_key, :string
    Transfer.all.map { |t| t.update(idempotency_key: SecureRandom.hex) }
  end
end
