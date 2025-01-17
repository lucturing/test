```ruby
  Account.eligible_for_1099_this_year.map do |account|
    Accounts::Generate1099Job.perform_later(id: account.id)
  end
```

This will trigger TP to generate the 1099s. Youll need to wait for them to generate it and the webhooks to come rolling in. Monitor the `tax_documents` table for them to all hit `ready_for_filing` status.

At this point, you can get a sample of 10 and review and send to CX for review. Once Brett's happy, we can trigger these for filing with the IRS.

```ruby
  TaxDocument.where(year: current_year).ready_for_filing.pluck(:id).map do |id|
    TaxDocuments::FilerJob.perform_later(id: id)
  end
```

This should trigger status changes via webhook. Once they all hit the `filed` state, the tax document updater is going to auto-rehost them and generate the `Statement` object that is visible to the user in our system. Once this is complete and we're happy and have spot checked things, we can notify all the account owners


```ruby
  Users::Tax1099NotifierJob.perform_later
```

This job will auto find all the statements from this year that havent notified, and send 1 email per user for N tax documents.
