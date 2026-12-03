package com.convention.user.config;

import com.convention.user.entity.Role;
import com.convention.user.entity.User;
import com.convention.user.repository.UserRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.CommandLineRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

@Component
public class DataInitializer implements CommandLineRunner {

    private static final Logger log = LoggerFactory.getLogger(DataInitializer.class);

    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;

    public DataInitializer(UserRepository userRepository, PasswordEncoder passwordEncoder) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    public void run(String... args) {
        // Seed default Admin if not present
        if (!userRepository.existsByEmail("admin@demo.com")) {
            User admin = new User();
            admin.setName("Super Admin");
            admin.setEmail("admin@demo.com");
            admin.setPassword(passwordEncoder.encode("Admin@123"));
            admin.setPhone("+1-555-0100");
            admin.setRole(Role.ADMIN);
            userRepository.save(admin);
            log.info("Default admin created: admin@demo.com / Admin@123");
        }

        // Seed demo customer if not present
        if (!userRepository.existsByEmail("customer@demo.com")) {
            User customer = new User();
            customer.setName("John Doe");
            customer.setEmail("customer@demo.com");
            customer.setPassword(passwordEncoder.encode("Customer@123"));
            customer.setPhone("+1-555-0199");
            customer.setRole(Role.CUSTOMER);
            userRepository.save(customer);
            log.info("Default customer created: customer@demo.com / Customer@123");
        }
    }
}
