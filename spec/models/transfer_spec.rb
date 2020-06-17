# == Schema Information
#
# Table name: transfers
#
#  id                    :bigint           not null, primary key
#  amount_in_cents       :integer          not null
#  from_type             :string           not null
#  process_at            :datetime
#  processed_at          :datetime
#  service               :string           not null
#  status                :string           default("hold"), not null
#  to_type               :string           not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  from_id               :integer          not null
#  scheduled_transfer_id :integer
#  to_id                 :integer          not null
#
# Indexes
#
#  index_transfers_on_from_id_and_from_type  (from_id,from_type)
#  index_transfers_on_process_at             (process_at)
#  index_transfers_on_processed_at           (processed_at)
#  index_transfers_on_scheduled_transfer_id  (scheduled_transfer_id)
#  index_transfers_on_status                 (status)
#  index_transfers_on_to_id_and_to_type      (to_id,to_type)
#

require 'rails_helper'

RSpec.describe Transfer, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
