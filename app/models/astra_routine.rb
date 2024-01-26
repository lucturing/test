# == Schema Information
#
# Table name: astra_routines
#
#  id                  :bigint           not null, primary key
#  active              :boolean          not null
#  amount_in_cents     :integer          not null
#  astra_created_at    :datetime         not null
#  astra_type          :string           not null
#  blocked             :boolean          not null
#  debit_fee_percent   :decimal(15, 2)   not null
#  name                :string           not null
#  payment_route       :string           not null
#  start_at            :datetime         not null
#  status              :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  astra_id            :string           not null
#  destination_id      :string           not null
#  destination_user_id :string           not null
#  source_id           :string           not null
#  transfer_id         :integer
#
# Indexes
#
#  index_astra_routines_on_astra_id        (astra_id) UNIQUE
#  index_astra_routines_on_destination_id  (destination_id)
#  index_astra_routines_on_source_id       (source_id)
#  index_astra_routines_on_transfer_id     (transfer_id)
#
class AstraRoutine < ApplicationRecord
  belongs_to :transfer, optional: true # the transfer the originated this
  has_one :astra_transfer,
          primary_key: :astra_id,
          foreign_key: :astra_routine_id
end
