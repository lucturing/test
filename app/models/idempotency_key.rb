# == Schema Information
#
# Table name: idempotency_keys
#
#  id         :bigint           not null, primary key
#  key        :string           not null
#  location   :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :integer
#
# Indexes
#
#  index_idempotency_keys_on_key      (key) UNIQUE
#  index_idempotency_keys_on_user_id  (user_id)
#
class IdempotencyKey < ApplicationRecord
  belongs_to :user, optional: :true
end
