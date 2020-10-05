require 'rails_helper'

RSpec.describe Treasury::Card do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:subject) { described_class.new }

  describe '#first_issue_idempotency_key' do
    it 'raises an exception if there isnt a person_id' do
      expect {
        subject.first_issue_idempotency_key(person_id: nil)
      }.to raise_error MissingRequiredFieldError
    end

    it 'returns a base64 of the expected string' do
      user.update(tp_person_id: 'abc123')
      expect(
        subject.first_issue_idempotency_key(person_id: user.tp_person_id)
      ).to eq Base64.encode64('abc123-first-issue')
    end
  end
end
