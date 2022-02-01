# == Schema Information
#
# Table name: statements
#
#  id                         :bigint           not null, primary key
#  access_token               :string
#  date                       :date             not null
#  name                       :string
#  original_url               :string
#  processed_notifications_at :datetime
#  scope                      :string           not null
#  url                        :string           not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  account_id                 :integer          not null
#
# Indexes
#
#  index_statements_on_access_token                   (access_token)
#  index_statements_on_account_id_and_date_and_scope  (account_id,date,scope) UNIQUE
#
require 'rails_helper'

RSpec.describe Statement, type: :model do
  let(:subject) { create(:statement) }
  let(:account) { subject.account }

  describe '#notify_owners' do
    it 'delivers an email for every account owner' do
      account.users.last.destroy
      account.users.map do |user|
        mailer = AccountMailer.monthly_statement(user: user, statement: subject)
        expect(mailer).to receive(:deliver)
        expect(AccountMailer).to receive(:monthly_statement).with(
          user: user, statement: subject
        ).and_return mailer
      end
      subject.notify_owners
    end

    it 'updates the processed flag' do
      expect(subject.processed_notifications_at).to eq nil
      subject.notify_owners
      expect(subject.processed_notifications_at).to_not eq nil
    end

    it 'doesnt deliver email if already processed' do
      subject.update(processed_notifications_at: Time.now.utc)
      expect(AccountMailer).to_not receive(:monthly_statement)
      subject.notify_owners
    end
  end
end
