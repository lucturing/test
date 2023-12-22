# == Schema Information
#
# Table name: cx_complaints
#
#  id                               :bigint           not null, primary key
#  complaint_origin                 :string           default("customer"), not null
#  creator_type                     :string           not null
#  cx_lead                          :string
#  date_of_complaint                :date             not null
#  date_of_resolution               :date
#  description                      :text             not null
#  escalate_to_piermont             :boolean          default(FALSE)
#  escalated_to_piermont_at         :datetime
#  raised_to_compliance             :boolean          default(FALSE), not null
#  received_by                      :string
#  reported_by                      :string
#  reported_to_regulatory_authority :boolean          default(FALSE)
#  resolution                       :text
#  status                           :string           not null
#  sub_tag                          :string
#  tag                              :string           not null
#  created_at                       :datetime         not null
#  updated_at                       :datetime         not null
#  conversation_id                  :integer
#  creator_id                       :integer          not null
#  requester_id                     :integer
#
# Indexes
#
#  index_cx_complaints_on_complaint_origin  (complaint_origin)
#
require 'rails_helper'

RSpec.describe CxComplaint, type: :model do
  it { should belong_to(:creator) }
  it { should have_many(:user_complaints) }
  it { should have_many(:trans) }
  it { should have_many(:undisputed_trans) }
  it { should have_many(:paid_out_by_zeta_trans) }
  it { should have_many(:users) }

  let(:requester) { create(:user) }
  let(:subject) { build(:cx_complaint, requester_id: requester.id) }

  describe '#update_fraud' do
    it 'updates fraud notifs when created' do
      subject.tag = 'Dispute'
      expect(Notifications::Event).to receive(:instrument).with(
        'fraud.update',
        user_id: requester.id
      )
      subject.save
    end
  end
end
