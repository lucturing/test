# == Schema Information
#
# Table name: payment_digest_objects
#
#  id                :bigint           not null, primary key
#  payment_type      :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  payment_digest_id :bigint           not null
#  payment_id        :bigint           not null
#
# Indexes
#
#  index_payment_digest_objects_on_payment_and_digest  (payment_id,payment_type,payment_digest_id) UNIQUE
#  index_payment_digest_objects_on_payment_digest_id   (payment_digest_id)
#
class PaymentDigestObject < ApplicationRecord
  belongs_to :payment_digest
  belongs_to :payment, polymorphic: :true

  validates_uniqueness_of :payment_digest, scope: %i[payment_id payment_type]
end
