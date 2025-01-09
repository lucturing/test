class EnrollInTaxDocUpdateWebhook < ActiveRecord::Migration[7.0]
  def change
    Webhooks::Register.new.enroll_one('tax_document.update')
  end
end
