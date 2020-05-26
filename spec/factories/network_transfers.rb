# == Schema Information
#
# Table name: network_transfers
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  initiator_type  :string           not null
#  source_type     :string           not null
#  status          :string           default("pending"), not null
#  target_type     :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  initiator_id    :integer          not null
#  source_id       :integer          not null
#  target_id       :integer          not null
#
# Indexes
#
#  index_network_transfers_on_initiator_id_and_initiator_type  (initiator_id,initiator_type)
#  index_network_transfers_on_source_id_and_source_type        (source_id,source_type)
#  index_network_transfers_on_status                           (status)
#  index_network_transfers_on_target_id_and_target_type        (target_id,target_type)
#

FactoryBot.define do
  factory :network_transfer do
    amount_in_cents { 10_000 }
    status { 'pending' }
  end
end
