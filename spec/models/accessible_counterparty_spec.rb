# == Schema Information
#
# Table name: accessible_counterparties
#
#  id              :bigint           not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  added_by_id     :integer          not null
#  counterparty_id :integer          not null
#  user_id         :integer          not null
#
# Indexes
#
#  index_accessible_counterparties_on_user_id_and_counterparty_id  (user_id,counterparty_id) UNIQUE
#

require 'rails_helper'

RSpec.describe AccessibleCounterparty, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
