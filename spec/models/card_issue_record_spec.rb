# == Schema Information
#
# Table name: card_issue_records
#
#  id                        :bigint           not null, primary key
#  disable_processing_set_at :datetime
#  fee_code                  :string
#  fee_override_reason       :string
#  idempotency_key           :string
#  notifications_sent_at     :datetime
#  processed_at              :datetime
#  skip_notifications        :boolean          default(FALSE)
#  template                  :string           default("standard"), not null
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  account_id                :integer
#  card_id                   :integer
#  card_product_id           :integer
#  companion_id              :integer
#  replaces_card_id          :integer
#  user_id                   :integer
#
# Indexes
#
#  index_card_issue_records_on_account_id_and_user_id  (account_id,user_id)
#  index_card_issue_records_on_card_id                 (card_id)
#  index_card_issue_records_on_idempotency_key         (idempotency_key) UNIQUE
#
require 'rails_helper'

RSpec.describe CardIssueRecord, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:subject) do
    described_class.new(user: user, account: account, idempotency_key: '1234')
  end

  it 'validates uniqueness of idempotency_key' do
    subject.save
    new_subject =
      described_class.new(user: user, account: account, idempotency_key: '1234')
    new_subject.save
    expect(new_subject.persisted?).to eq false
  end

  describe '#enqueue_issuing' do
    it 'is not called after create' do
      expect(subject).to_not receive(:enqueue_issuing)
      subject.save
    end

    it 'is not called after save' do
      subject.save
      expect(subject).to_not receive(:enqueue_issuing)
      subject.update(idempotency_key: '4321')
    end
  end
end
