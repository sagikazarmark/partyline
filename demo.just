set default-list

# Run the example checks and package all three Workers.
ci:
    just e2e-examples browser examples::package-all
