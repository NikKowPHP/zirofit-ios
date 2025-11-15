import XCTest
@testable import ZiroFit

final class LoginViewModelTests: XCTestCase {
    
    func testSignInValidation() {
        let viewModel = LoginViewModel()
        viewModel.email = "test@example.com"
        viewModel.password = "password123"
        XCTAssertTrue(viewModel.isFormValid, "Sign in form should be valid when email and password are set")
    }
    
    func testSignUpValidationRequiresNames() {
        let viewModel = LoginViewModel()
        viewModel.mode = .signUp
        viewModel.email = "trainer@example.com"
        viewModel.password = "secret123"
        
        XCTAssertFalse(viewModel.isFormValid, "Sign up should be invalid without first and last name")
        
        viewModel.firstName = "Test"
        viewModel.lastName = "Trainer"
        XCTAssertTrue(viewModel.isFormValid, "Sign up form should be valid once all required fields are set")
    }
    
    func testToggleModeClearsErrors() {
        let viewModel = LoginViewModel()
        viewModel.errorMessage = "Some Error"
        viewModel.toggleMode()
        XCTAssertNil(viewModel.errorMessage, "Toggling mode should clear any previous error state")
    }
}

