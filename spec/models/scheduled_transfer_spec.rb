# == Schema Information
#
# Table name: scheduled_transfers
#
#  id              :bigint           not null, primary key
#  amount_in_cents :integer          not null
#  day_one         :integer
#  day_two         :integer
#  deleted_at      :datetime
#  frequency       :string           not null
#  from_type       :string           not null
#  month_one       :integer
#  month_two       :integer
#  to_type         :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  creator_id      :integer          not null
#  deleted_by_id   :integer
#  from_id         :integer          not null
#  to_id           :integer          not null
#
# Indexes
#
#  index_scheduled_transfers_on_creator_id             (creator_id)
#  index_scheduled_transfers_on_frequency              (frequency)
#  index_scheduled_transfers_on_from_id_and_from_type  (from_id,from_type)
#  index_scheduled_transfers_on_to_id_and_to_type      (to_id,to_type)
#

require 'rails_helper'

RSpec.describe ScheduledTransfer, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
