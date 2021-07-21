require 'rails_helper'

RSpec.describe FboMigration::Migrator do
  let(:user) { create :user }
  subject { described_class.new(user: user, status: status) }

  context 'without an existing FBO pending migration' do
    let(:status) { FboPendingMigration.statuses[:unstarted] }

    it 'raises an error' do
      expect { subject.process }.to raise_error(
        described_class::Error,
        "User #{user.id} has not yet opted in"
      )
    end
  end

  context 'with an opted-in FBO migration' do
    let!(:migration) do
      user.create_fbo_pending_migration(
        ssn_token: 'tkn_1234567890',
        ssn_last_4: '4321'
      )
    end

    describe 'simple status update' do
      let(:status) { FboPendingMigration.statuses[:started] }
      it 'updates the FboPendingMigration status' do
        expect { subject.process }.to(
          change { migration.status }.from('unstarted').to('started')
        )
      end
    end

    describe 'settings migration' do
      let(:status) { FboPendingMigration.statuses[:settings_started] }
      pending
    end

    describe 'funding migration' do
      let(:status) { FboPendingMigration.statuses[:funding_started] }
      pending
    end

    describe 'move money' do
      let(:status) { FboPendingMigration.statuses[:move_money_started] }
      pending
    end

    describe 'unknown' do
      let(:status) { 'lolwat' }

      it 'raises an error' do
        expect { subject.process }.to raise_error(
          described_class::Error,
          "Don't know how to handle status lolwat"
        )
      end
    end
  end
end
