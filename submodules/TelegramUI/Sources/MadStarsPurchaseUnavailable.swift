import Foundation
import UIKit
import AsyncDisplayKit
import Display
import AccountContext

final class MadStarsPurchaseUnavailableController: ViewController {
    private var didClose = false

    init() {
        super.init(navigationBarPresentationData: nil)
        self.statusBar.statusBarStyle = .Ignore
    }

    required init(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadDisplayNode() {
        self.displayNode = ASDisplayNode()
        self.displayNode.backgroundColor = .clear
        self.displayNode.isUserInteractionEnabled = false
        self.displayNodeDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if self.didClose {
            return
        }
        self.didClose = true
        DispatchQueue.main.async { [weak self] in
            self?.close()
        }
    }

    private func close() {
        if let navigationController = self.navigationController as? NavigationController {
            navigationController.filterController(self, animated: false)
        } else {
            self.dismiss(animated: false, completion: nil)
        }
    }
}
