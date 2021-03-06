class AddIdempotencyKeyToAccountApplications < ActiveRecord::Migration[6.0]
  def change
    add_column :account_applications, :idempotency_key, :string
    AccountApplication.all.map do |app|
      app.update(idempotency_key: SecureRandom.hex)
    end
  end
end
