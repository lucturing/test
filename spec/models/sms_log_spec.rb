# == Schema Information
#
# Table name: sms_logs
#
#  id           :bigint           not null, primary key
#  message      :string           not null
#  phone_number :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  recipient_id :integer          not null
#
# Indexes
#
#  index_sms_logs_on_recipient_id  (recipient_id)
#

require 'rails_helper'

RSpec.describe SmsLog, type: :model do
  let(:log) { build(:sms_log) }

  it { is_expected.to validate_presence_of(:message) }
  it { is_expected.to validate_presence_of(:phone_number) }
  it { is_expected.to validate_presence_of(:recipient_id) }

  it 'belongs to a recipient user' do
    expect(log.recipient).to be_a User
  end
end
