package com.sbc.repository;

import com.sbc.model.Business;

class InMemoryBusinessRepositoryContractTest extends BusinessRepositoryContract {

    @Override
    protected IBusinessRepository createEmptyRepository() {
        IBusinessRepository repository = new InMemoryBusinessRepository();
        repository.findAll().stream().map(Business::getId).forEach(repository::deleteById);
        return repository;
    }
}
