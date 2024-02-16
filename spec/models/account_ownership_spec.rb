# == Schema Information
#
# Table name: account_ownerships
#
#  id              :bigint           not null, primary key
#  role            :string           default("owner")
#  tx_risk_last_1  :integer
#  tx_risk_last_10 :integer
#  tx_risk_last_20 :integer
#  tx_risk_last_5  :integer
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :integer          not null
#  astra_id        :string
#  tp_owner_id     :string
#  user_id         :integer          not null
#
# Indexes
#
#  index_account_ownerships_on_astra_id                (astra_id)
#  index_account_ownerships_on_tp_owner_id             (tp_owner_id)
#  index_account_ownerships_on_user_id_and_account_id  (user_id,account_id) UNIQUE
#

require 'rails_helper'

RSpec.describe AccountOwnership, type: :model do
  it { should belong_to(:user) }
  it { should belong_to(:account) }

  describe 'role' do
    let(:ao) do
      build :account_ownership, user: create(:user), account: create(:account)
    end
    it 'defaults to "owner"' do
      expect(ao.role).to eq 'owner'
    end
  end
end
