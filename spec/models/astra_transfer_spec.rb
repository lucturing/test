# == Schema Information
#
# Table name: astra_transfers
#
#  id                        :bigint           not null, primary key
#  amount_in_cents           :integer          not null
#  astra_settlement_reason   :string
#  astra_updated_at          :datetime
#  estimated_clearing_date   :datetime
#  failure_reason            :string
#  initiated_at              :datetime
#  payment_type              :string           not null
#  routine_name              :string
#  routine_type              :string
#  status                    :string           not null
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  astra_destination_id      :string           not null
#  astra_destination_user_id :string           not null
#  astra_id                  :string           not null
#  astra_routine_id          :integer
#  astra_source_id           :string           not null
#  client_correlation_id     :string
#  routine_id                :string
#
# Indexes
#
#  index_astra_transfers_on_astra_id          (astra_id) UNIQUE
#  index_astra_transfers_on_astra_routine_id  (astra_routine_id)
#
require 'rails_helper'

RSpec.describe AstraTransfer, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
