# == Schema Information
#
# Table name: payment_digests
#
#  id           :bigint           not null, primary key
#  delivered_at :datetime
#  process_date :date
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :bigint           not null
#
# Indexes
#
#  index_payment_digests_on_user_id  (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
class PaymentDigest < ApplicationRecord
  belongs_to :user
  has_many :payment_digest_objects
  has_many :payments, through: :payment_digest_objects
end
