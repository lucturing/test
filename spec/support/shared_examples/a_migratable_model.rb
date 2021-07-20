RSpec.shared_examples 'a migratable model' do
  describe '#start_migration_to!' do
    pending
  end

  describe '#complete_migration_to!' do
    pending
  end

  describe '.record_migration!' do
    it 'is successful with two unmigrated models of the same class' do
      expect {
        described_class.record_migration!(from: first_record, to: second_record)
      }.to_not raise_error
      expect(first_record.reload.migrated_to).to eq second_record
      expect(second_record.reload.migrated_from).to eq first_record
    end

    it 'is unsuccessful with two unmigrated models of different classes' do
      different_record =
        first_record.is_a?(Account) ? create(:team) : create(:account)
      expect {
        described_class.record_migration!(
          from: first_record,
          to: different_record
        )
      }.to raise_error(
        Migratable::InvalidMigration,
        "To and from must both be instances of Account. You provided: #{first_record.class} ##{first_record.id} (from), #{different_record.class} ##{different_record.id} (to)"
      )
      expect(first_record.reload.migrated_to).to be_nil
    end

    it 'cannot be migrated to a model that already has a migration to it' do
      described_class.record_migration!(
        to: create(:account),
        from: second_record
      )

      expect {
        described_class.record_migration!(to: first_record, from: second_record)
      }.to raise_error(
        Migratable::InvalidMigration,
        'Validation failed: From has already been taken'
      )
      expect(first_record.reload.migrated_from).to be_nil
    end

    it 'cannot be migrated from a model that already has a migration from it' do
      described_class.record_migration!(
        to: second_record,
        from: create(:account)
      )

      expect {
        described_class.record_migration!(to: second_record, from: first_record)
      }.to raise_error(
        Migratable::InvalidMigration,
        'Validation failed: To has already been taken'
      )
      expect(first_record.reload.migrated_from).to be_nil
    end

    it 'does not allow migrated_from and migrated_to to be the same' do
      expect {
        described_class.record_migration!(
          from: second_record,
          to: second_record
        )
      }.to raise_error(
        Migratable::InvalidMigration,
        "Validation failed: To can't be the same as from"
      )
      expect(first_record.reload.migrated_to).to be_nil
      expect(second_record.reload.migrated_to).to be_nil
    end
  end
end
