require 'rails_helper'

RSpec.describe Teams::Upserter do
  describe '#upsert' do
    let!(:account) { create :account }
    let!(:team) { create :team }

    context 'team already exists' do
      subject do
        described_class.new(
          team,
          accounts: [account],
          members: account.users,
          name: 'Coolest Cats',
          creator: account.users.first
        )
      end

      let(:updater) { instance_double('Teams::Updater', update: true) }

      it 'delegates to Teams::Updater' do
        expect(Teams::Updater).to receive(:new).with(
          team,
          name: 'Coolest Cats', accounts: [account], members: account.users
        ).and_return(updater)

        subject.upsert
      end
    end

    context 'team does not yet exist' do
      subject do
        described_class.new(
          nil,
          accounts: [account],
          members: account.users,
          name: 'Coolest Cats',
          creator: account.users.first
        )
      end

      let(:updater) { instance_double('Teams::Creator', create: true) }

      it 'delegates to Teams::Creator' do
        expect(Teams::Creator).to receive(:new).with(
          name: 'Coolest Cats',
          accounts: [account],
          members: account.users,
          creator: account.users.first
        ).and_return(updater)

        subject.upsert
      end
    end
  end
end
